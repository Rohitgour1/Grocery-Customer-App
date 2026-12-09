import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

/// The "Choose Variant" sheet (Figma 1979:7440) is a variant list that grows an
/// add-on section in the food module. These pin the half that does not need the
/// network: the sheet is a plain variant list wherever there are no add-ons, and
/// the band it shares with the product page still draws flush inside it.
///
/// The fetch itself is uncovered — `sendApiRequest` owns its `http` client with
/// no seam to stub — so a non-food module is used here, where the sheet does not
/// fetch at all.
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

  ProductListItem pizzaWith(List<Variants> variants) =>
      ProductListItem(id: "1", name: "Pizza")
        ..variants = variants
        ..sellerId = "7"
        ..isUnlimitedStock = "1"
        ..totalAllowedQuantity = "10";

  Map<String, dynamic> option(String name, num price) => <String, dynamic>{
    'id': name.hashCode.toString(),
    'price': price,
    'status': 1,
    'translations': <String, dynamic>{'lang': 'en', 'name': name},
  };

  Map<String, dynamic> groupOf(String name, List<Map<String, dynamic>> opts) =>
      <String, dynamic>{
        'id': name.hashCode.toString(),
        'selection_type': 'multiple',
        'max_select': 5,
        'status': 1,
        'translations': <String, dynamic>{'lang': 'en', 'name': name},
        'options': opts,
      };

  Future<void> session(String moduleId) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Constant.session = SessionManager(
      prefs: await SharedPreferences.getInstance(),
    );
    Constant.session.setModuleId(moduleId, isRefresh: false);
  }

  Widget host({required Widget child}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>(create: (_) => LanguageProvider()),
        ChangeNotifierProvider<CartListProvider>(create: (_) => CartListProvider()),
        ChangeNotifierProvider<CartProvider>(create: (_) => CartProvider()),
      ],
      child: MaterialApp(
        // CustomCheckbox resolves its border through
        // `navigatorKey.currentContext!`, so the app under test has to own that
        // key or the checkbox throws before it paints.
        navigatorKey: navigatorKey,
        theme: buildKigenTheme(Brightness.light),
        home: Scaffold(body: child),
      ),
    );
  }

  testWidgets('outside the food module the sheet stays a variant list', (
    WidgetTester tester,
  ) async {
    // Grocery: no add-ons exist, so the sheet neither fetches nor rules off a
    // section it has nothing to put in.
    await session("1");

    await tester.pumpWidget(
      host(
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showChooseVariantBottomSheet(
              context,
              pizzaWith(<Variants>[
                variantOf("11", "Small", "25"),
                variantOf("12", "Large", "55"),
              ]),
            ),
            child: const Text("open"),
          ),
        ),
      ),
    );

    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();

    expect(find.text("Small"), findsOneWidget);
    expect(find.text("Large"), findsOneWidget);
    // The static heading belongs to the food layout only; grocery keeps the
    // plain "Choose Variant" bar and nothing under it.
    expect(find.text("customize_in_your_way"), findsNothing);
    expect(find.text("choose_variant_subtitle"), findsNothing);
  });

  testWidgets('grocery variant rows keep their add control, not a radio', (
    WidgetTester tester,
  ) async {
    await session("1");

    await tester.pumpWidget(
      host(
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showChooseVariantBottomSheet(
              context,
              pizzaWith(<Variants>[variantOf("11", "Small", "25")]),
            ),
            child: const Text("open"),
          ),
        ),
      ),
    );

    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();

    expect(find.byType(CustomRadio<bool>), findsNothing);
  });

  testWidgets('food variant rows are radios — one variant, not a basket', (
    WidgetTester tester,
  ) async {
    await session(Constant.foodModuleId);

    await tester.pumpWidget(
      host(
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showChooseVariantBottomSheet(
              context,
              pizzaWith(<Variants>[
                variantOf("11", "Small", "25"),
                variantOf("12", "Large", "55"),
              ]),
            ),
            child: const Text("open"),
          ),
        ),
      ),
    );

    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();

    expect(find.text("Small"), findsOneWidget);
    expect(find.text("Large"), findsOneWidget);
    expect(find.byType(CustomRadio<bool>), findsNWidgets(2));
  });

  testWidgets('an out-of-stock food variant shows no radio to select', (
    WidgetTester tester,
  ) async {
    await session(Constant.foodModuleId);

    final ProductListItem product =
        pizzaWith(<Variants>[
          Variants(
            id: "11",
            status: "1",
            measurement: "Small",
            price: "25",
            discountedPrice: "0",
            stock: "0",
          ),
        ])..isUnlimitedStock = "0";

    await tester.pumpWidget(
      host(
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showChooseVariantBottomSheet(context, product),
            child: const Text("open"),
          ),
        ),
      ),
    );

    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();

    expect(find.byType(CustomRadio<bool>), findsNothing);
  });

  testWidgets('food heads the variant list with a static title and subtitle', (
    WidgetTester tester,
  ) async {
    await session(Constant.foodModuleId);

    await tester.pumpWidget(
      host(
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showChooseVariantBottomSheet(
              context,
              pizzaWith(<Variants>[variantOf("11", "Small", "25")]),
            ),
            child: const Text("open"),
          ),
        ),
      ),
    );

    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();

    // The bar names the sheet, the heading names the section — not the same
    // words twice.
    // No language file is loaded under test, so getTranslatedValue falls back
    // to the key — assert on those rather than on English copy.
    expect(find.text("customize_in_your_way"), findsOneWidget);
    expect(find.text("choose_variant"), findsOneWidget);
    expect(find.text("choose_variant_subtitle"), findsOneWidget);
  });

  Future<void> openFoodSheet(
    WidgetTester tester,
    List<Variants> variants,
  ) async {
    await session(Constant.foodModuleId);
    await tester.pumpWidget(
      host(
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () =>
                showChooseVariantBottomSheet(context, pizzaWith(variants)),
            child: const Text("open"),
          ),
        ),
      ),
    );
    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();
  }

  testWidgets('food gets the action bar; other modules do not', (
    WidgetTester tester,
  ) async {
    await openFoodSheet(tester, <Variants>[variantOf("11", "Small", "25")]);
    expect(find.textContaining("add_to_cart"), findsOneWidget);

    await session("1");
    await tester.pumpWidget(
      host(
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showChooseVariantBottomSheet(
              context,
              pizzaWith(<Variants>[variantOf("11", "Small", "25")]),
            ),
            child: const Text("open"),
          ),
        ),
      ),
    );
    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();
    expect(find.textContaining("add_to_cart"), findsNothing);
  });

  testWidgets('the first in-stock variant is preselected and priced', (
    WidgetTester tester,
  ) async {
    await openFoodSheet(tester, <Variants>[
      variantOf("11", "Small", "25"),
      variantOf("12", "Large", "55"),
    ]);

    // Small is picked, so the bar prices Small rather than nothing.
    expect(find.textContaining("25"), findsWidgets);
    expect(find.text("1"), findsOneWidget);
  });

  testWidgets('the total follows the variant the shopper picks', (
    WidgetTester tester,
  ) async {
    await openFoodSheet(tester, <Variants>[
      variantOf("11", "Small", "25"),
      variantOf("12", "Large", "55"),
    ]);

    await tester.tap(find.byType(CustomRadio<bool>).last);
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.textContaining("add_to_cart")).data,
      contains("55"),
    );
  });

  testWidgets('quantity multiplies the total and floors at one', (
    WidgetTester tester,
  ) async {
    await openFoodSheet(tester, <Variants>[variantOf("11", "Small", "25")]);

    // Minus at 1 is inert — the bar would otherwise offer to add nothing.
    await tester.tap(find.byKey(const Key("sheet_qty_minus")));
    await tester.pumpAndSettle();
    expect(find.text("1"), findsOneWidget);
    expect(
      tester.widget<Text>(find.textContaining("add_to_cart")).data,
      contains("25"),
    );

    await tester.tap(find.byKey(const Key("sheet_qty_plus")));
    await tester.pumpAndSettle();
    expect(find.text("2"), findsOneWidget);
    expect(
      tester.widget<Text>(find.textContaining("add_to_cart")).data,
      contains("50"),
    );
  });

  testWidgets('the sheet caps at 70% of the screen and scrolls inside it', (
    WidgetTester tester,
  ) async {
    await session("1");

    // Far more variants than fit: the sheet must stop at the cap rather than
    // growing to the full screen.
    final List<Variants> many = List<Variants>.generate(
      20,
      (int i) => variantOf("$i", "Pack $i", "25"),
    );

    await tester.pumpWidget(
      host(
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showChooseVariantBottomSheet(context, pizzaWith(many)),
            child: const Text("open"),
          ),
        ),
      ),
    );

    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();

    final double screenHeight = tester.view.physicalSize.height /
        tester.view.devicePixelRatio;
    final double sheetHeight = tester.getSize(find.byType(BottomSheetTopBar).first).height +
        tester.getSize(find.byType(ListView).first).height;

    // Measured at exactly the cap: without the constraint the sheet takes the
    // whole 600, so this discriminates rather than passing on a short list.
    expect(sheetHeight, lessThanOrEqualTo(screenHeight * 0.7 + 1));
    expect(find.byType(ListView), findsOneWidget);
  });

  testWidgets('the shared band draws flush when the sheet supplies the inset', (
    WidgetTester tester,
  ) async {
    await session(Constant.foodModuleId);

    final List<AddonGroup> groups = parseAddonGroupList(<Map<String, dynamic>>[
      groupOf('Formal Toppings', <Map<String, dynamic>>[
        option('Butter Cubes', 50),
      ]),
    ]);

    await tester.pumpWidget(
      host(
        child: BlocProvider<AddonSelectionCubit>(
          create: (_) => AddonSelectionCubit(groups: groups),
          child: AddonGroupBand(group: groups.first, padding: EdgeInsets.zero),
        ),
      ),
    );
    await tester.pump();

    expect(find.text("Formal Toppings"), findsOneWidget);
    expect(find.text("Butter Cubes"), findsOneWidget);

    // Flush: the sheet's own 16 is the only inset, so the band adds none.
    final Padding inset = tester.widget<Padding>(
      find
          .descendant(
            of: find.byType(AddonGroupBand),
            matching: find.byType(Padding),
          )
          .first,
    );
    expect(inset.padding, EdgeInsets.zero);
  });
}

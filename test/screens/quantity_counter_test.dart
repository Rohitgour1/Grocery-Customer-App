import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

/// The one counter (Figma 347:5530). Every quantity control in the app is this
/// widget, so these pin the spec rather than any one screen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget host(Widget child) => MultiProvider(
    providers: [
      ChangeNotifierProvider<LanguageProvider>(create: (_) => LanguageProvider()),
      ChangeNotifierProvider<CartListProvider>(create: (_) => CartListProvider()),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      theme: buildKigenTheme(Brightness.light),
      home: Scaffold(body: child),
    ),
  );

  Widget counter({int quantity = 4}) => const CartQuantityStepper(
    productId: "1",
    productVariantId: "11",
    sellerId: "7",
    isUnlimitedStock: true,
    maximumAllowedQuantity: 10,
    availableStock: 10,
  ).copyForTest(quantity);

  testWidgets('the pill matches the spec: primary fill, radius 8, pad 4', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(host(counter()));

    final Container pill = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(CartQuantityStepper),
            matching: find.byType(Container),
          )
          .first,
    );
    final BoxDecoration decoration = pill.decoration as BoxDecoration;

    expect(pill.padding, const EdgeInsets.all(4));
    expect(
      decoration.borderRadius,
      BorderRadius.circular(8),
    );
    expect(
      decoration.color,
      KigenColors.light().component.buttonPrimaryBackgroundDefault,
    );
  });

  testWidgets('the pill hugs its content instead of filling the card', (
    WidgetTester tester,
  ) async {
    // Boxed in a wide parent: a stretching counter would take all 400.
    await tester.pumpWidget(
      host(SizedBox(width: 400, child: Row(children: [counter()]))),
    );

    final Size size = tester.getSize(find.byType(CartQuantityStepper));
    expect(size.width, lessThan(150));
  });

  testWidgets('the count is 14px ExtraBold on the primary foreground', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(host(counter(quantity: 4)));

    final Text count = tester.widget<Text>(find.text("4"));

    expect(count.style?.fontSize, 14);
    expect(count.style?.fontWeight, FontWeight.w800);
    expect(
      count.style?.color,
      KigenColors.light().component.buttonPrimaryForegroundDefault,
    );
  });
}

extension on CartQuantityStepper {
  /// The widget reads its count from the provider unless told one; the tests
  /// above care about the chrome, not the lookup.
  CartQuantityStepper copyForTest(int q) => CartQuantityStepper(
    productId: productId,
    productVariantId: productVariantId,
    sellerId: sellerId,
    isUnlimitedStock: isUnlimitedStock,
    maximumAllowedQuantity: maximumAllowedQuantity,
    availableStock: availableStock,
    quantity: q,
  );
}

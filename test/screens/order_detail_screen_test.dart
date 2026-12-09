import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/theme/kigen/kigen_theme.dart';

class MockCurrentOrderProvider extends CurrentOrderProvider {
  @override
  Future getCurrentOrder({
    required Map<String, String> params,
    required BuildContext context,
  }) async {
    return null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('OrderDetailScreen mounts without assertion or dirty state errors', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    Constant.session = SessionManager(prefs: prefs);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LanguageProvider>(
            create: (_) => LanguageProvider(),
          ),
          ChangeNotifierProvider<OrderInvoiceProvider>(
            create: (_) => OrderInvoiceProvider(),
          ),
          ChangeNotifierProvider<CurrentOrderProvider>(
            create: (_) => MockCurrentOrderProvider(),
          ),
        ],
        child: MaterialApp(
          theme: buildKigenTheme(Brightness.light),
          home: const OrderDetailScreen(
            orderId: '695',
            from: 'active',
          ),
        ),
      ),
    );

    // Initial build
    await tester.pump();
    expect(find.byType(OrderDetailScreen), findsOneWidget);

    // Run post frame callbacks
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(OrderDetailScreen), findsOneWidget);
  });
}

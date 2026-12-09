import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

/// Quick Delivery's card (Figma 2337:10491) stands in for the slot picker when
/// a module carries a single express slot.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget host(Widget child) => MultiProvider(
    providers: [
      ChangeNotifierProvider<LanguageProvider>(create: (_) => LanguageProvider()),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      theme: buildKigenTheme(Brightness.light),
      home: Scaffold(body: child),
    ),
  );

  testWidgets('minutes render as minutes', (WidgetTester tester) async {
    await tester.pumpWidget(
      host(const QuickDeliveryCard(durationMinutes: 12, itemCount: 12)),
    );

    expect(find.textContaining("12 minutes"), findsOneWidget);
    expect(find.text("shipment_of 12 items"), findsOneWidget);
  });

  testWidgets('a whole number of hours folds up', (WidgetTester tester) async {
    await tester.pumpWidget(
      host(const QuickDeliveryCard(durationMinutes: 1200, itemCount: 1)),
    );

    // 1200 reads "20 hours", never "1200 minutes".
    expect(find.textContaining("20 hours"), findsOneWidget);
    expect(find.textContaining("1200"), findsNothing);
  });

  testWidgets('a part hour stays in minutes', (WidgetTester tester) async {
    await tester.pumpWidget(
      host(const QuickDeliveryCard(durationMinutes: 90, itemCount: 3)),
    );

    expect(find.textContaining("90 minutes"), findsOneWidget);
  });

  testWidgets('the duration is a separate span so it can be coloured', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      host(const QuickDeliveryCard(durationMinutes: 15, itemCount: 2)),
    );

    // Text.rich nests its own wrapper, so walk rather than index.
    final List<TextSpan> spans = <TextSpan>[];
    void collect(InlineSpan span) {
      if (span is TextSpan) {
        spans.add(span);
        span.children?.forEach(collect);
      }
    }

    for (final RichText r in tester.widgetList<RichText>(
      find.byType(RichText),
    )) {
      collect(r.text);
    }

    final Iterable<TextSpan> leaves = spans.where(
      (TextSpan s) => s.text != null && s.text!.isNotEmpty,
    );

    expect(
      leaves.any((TextSpan s) => s.text!.contains("delivered_in")),
      isTrue,
    );

    final TextSpan duration = leaves.firstWhere(
      (TextSpan s) => s.text == "15 minutes",
    );
    // Green, not the body colour — that split is the whole point of Text.rich.
    expect(
      duration.style?.color,
      KigenColors.light().semantic.statusSuccessForeground,
    );
  });
}

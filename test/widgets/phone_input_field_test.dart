import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

void main() {
  testWidgets('premiumPhoneInputField disables picker and hides chevron when countryEnabled is false', (
    WidgetTester tester,
  ) async {
    final controller = TextEditingController(text: '9876543210');

    await tester.pumpWidget(
      MaterialApp(
        theme: buildKigenTheme(Brightness.light),
        home: Scaffold(
          body: Builder(
            builder: (context) => premiumPhoneInputField(
              context,
              controller: controller,
              hintText: 'Enter phone number',
              onCountryChanged: (_) {},
              countryEnabled: false,
              fieldEnabled: false,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify keyboard_arrow_down is not rendered when countryEnabled is false
    expect(find.byIcon(Icons.keyboard_arrow_down), findsNothing);

    // Verify tapping the country box does not open the dialog
    final countryPickerFinder = find.byType(CountryCodePicker);
    expect(countryPickerFinder, findsOneWidget);
    await tester.tap(countryPickerFinder, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('premiumPhoneInputField enables picker and shows chevron when countryEnabled is true', (
    WidgetTester tester,
  ) async {
    final controller = TextEditingController(text: '');

    await tester.pumpWidget(
      MaterialApp(
        theme: buildKigenTheme(Brightness.light),
        home: Scaffold(
          body: Builder(
            builder: (context) => premiumPhoneInputField(
              context,
              controller: controller,
              hintText: 'Enter phone number',
              onCountryChanged: (_) {},
              countryEnabled: true,
              fieldEnabled: true,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify keyboard_arrow_down is rendered when countryEnabled is true
    expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
  });

  testWidgets('premiumPhoneInputField restricts input to maximum 15 digits', (
    WidgetTester tester,
  ) async {
    final controller = TextEditingController(text: '');

    await tester.pumpWidget(
      MaterialApp(
        theme: buildKigenTheme(Brightness.light),
        home: Scaffold(
          body: Builder(
            builder: (context) => premiumPhoneInputField(
              context,
              controller: controller,
              hintText: 'Enter phone number',
              onCountryChanged: (_) {},
              countryEnabled: true,
              fieldEnabled: true,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final textFormField = find.byType(TextFormField);
    expect(textFormField, findsOneWidget);

    await tester.enterText(textFormField, '12345678901234567890');
    await tester.pumpAndSettle();

    // Verify it is truncated to exactly 15 digits
    expect(controller.text, '123456789012345');
    expect(controller.text.length, 15);
  });
}

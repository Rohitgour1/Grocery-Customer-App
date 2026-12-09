import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

void main() {
  testWidgets(
    'Bouncing fires onTap on blank space, not only on painted children',
    (WidgetTester tester) async {
      int taps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: Bouncing(
                onTap: () => taps++,
                child: const SizedBox(
                  key: Key('card'),
                  width: 300,
                  height: 120,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Text('Pizza'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      // Bottom-right corner: empty space far from the text, like a product row's gap.
      final Rect box = tester.getRect(find.byKey(const Key('card')));
      await tester.tapAt(box.bottomRight - const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(taps, 1);
    },
  );
}

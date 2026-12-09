import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/generalWidgets/widgets.dart';
import 'package:project/theme/kigen/kigen_colors.dart';

import '../../helpers/pump_app.dart';

/// The `Container` the button paints, reached through its own `GestureDetector`
/// so nothing the harness adds above it can be picked up by mistake.
BoxDecoration _decorationOf(WidgetTester tester) {
  final Container container = tester.widget<Container>(
    find
        .descendant(
          of: find.byType(GestureDetector),
          matching: find.byType(Container),
        )
        .first,
  );
  return container.decoration! as BoxDecoration;
}

void main() {
  group('gradientBtnWidget', () {
    testWidgets('fires the callback when enabled', (tester) async {
      var tapped = false;

      await pumpApp(
        tester,
        Builder(
          builder: (context) => gradientBtnWidget(
            context,
            8,
            title: 'Place Order',
            callback: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.byType(GestureDetector));
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets('swallows the tap when disabled', (tester) async {
      var tapped = false;

      await pumpApp(
        tester,
        Builder(
          builder: (context) => gradientBtnWidget(
            context,
            8,
            title: 'Place Order',
            enabled: false,
            callback: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.byType(GestureDetector));
      await tester.pump();

      // The guard is inside onTap, not a null handler — the GestureDetector
      // still receives the tap, it just refuses to act on it.
      expect(tapped, isFalse);
    });

    testWidgets('paints solid brand when enabled', (tester) async {
      late KigenColors colors;

      await pumpApp(
        tester,
        Builder(
          builder: (context) {
            colors = context.colors;
            return gradientBtnWidget(
              context,
              8,
              title: 'Place Order',
              callback: () {},
            );
          },
        ),
      );

      final BoxDecoration decoration = _decorationOf(tester);

      expect(decoration.color, colors.brandBackgroundDefault);
      // The name is a leftover: this button used to carry a two-stop brand
      // gradient. Nothing paints one now, and a reintroduced gradient would
      // sit here.
      expect(decoration.gradient, isNull);
    });

    testWidgets('paints the disabled grey when disabled', (tester) async {
      late KigenColors colors;

      await pumpApp(
        tester,
        Builder(
          builder: (context) {
            colors = context.colors;
            return gradientBtnWidget(
              context,
              8,
              title: 'Place Order',
              enabled: false,
              callback: () {},
            );
          },
        ),
      );

      expect(
        _decorationOf(tester).color,
        colors.foregroundTertiary.withValues(alpha: 0.45),
      );
    });

    testWidgets('an explicit colour overrides the brand fill', (tester) async {
      await pumpApp(
        tester,
        Builder(
          builder: (context) => gradientBtnWidget(
            context,
            8,
            title: 'Place Order',
            color: Colors.white,
            callback: () {},
          ),
        ),
      );

      expect(_decorationOf(tester).color, Colors.white);
    });

    testWidgets('an explicit colour does not survive being disabled', (
      tester,
    ) async {
      late KigenColors colors;

      await pumpApp(
        tester,
        Builder(
          builder: (context) {
            colors = context.colors;
            return gradientBtnWidget(
              context,
              8,
              title: 'Place Order',
              color: Colors.white,
              enabled: false,
              callback: () {},
            );
          },
        ),
      );

      // Disabled wins over the caller's colour — otherwise the two cart
      // stepper buttons, which pass Colors.white, would look enabled while
      // refusing to respond.
      expect(
        _decorationOf(tester).color,
        colors.foregroundTertiary.withValues(alpha: 0.45),
      );
    });

    testWidgets('renders the title, and otherWidgets replaces it', (
      tester,
    ) async {
      await pumpApp(
        tester,
        Builder(
          builder: (context) => gradientBtnWidget(
            context,
            8,
            title: 'Place Order',
            callback: () {},
          ),
        ),
      );

      expect(find.text('Place Order'), findsOneWidget);

      await pumpApp(
        tester,
        Builder(
          builder: (context) => gradientBtnWidget(
            context,
            8,
            title: 'Place Order',
            otherWidgets: const Icon(Icons.add),
            callback: () {},
          ),
        ),
      );

      expect(find.text('Place Order'), findsNothing);
      expect(find.byIcon(Icons.add), findsOneWidget);
    });
  });
}

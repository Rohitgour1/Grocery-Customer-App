import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/helper/utils/generalImports.dart';

/// Figma 1956:7103 (paid) and 1956:7410 (free) are the same item card drawn
/// with and without a pricing column. That rule is the whole difference between
/// the two frames, so it is what these tests pin: get it backwards and a free
/// group grows a stray amount, or a paid one hides what it costs.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProductData productWith(List<Map<String, dynamic>> groups) =>
      ProductData.fromProductListItem(
        ProductListItem(id: "1", name: "Pizza"),
      )..addonGroups = parseAddonGroupList(groups);

  Map<String, dynamic> option(String name, num price) => <String, dynamic>{
    'id': name.hashCode.toString(),
    'price': price,
    'status': 1,
    'translations': <String, dynamic>{'lang': 'en', 'name': name},
  };

  Map<String, dynamic> groupOf(
    String name,
    String selectionType,
    List<Map<String, dynamic>> options, {
    int maxSelect = 5,
  }) => <String, dynamic>{
    'id': name.hashCode.toString(),
    'selection_type': selectionType,
    'max_select': maxSelect,
    'status': 1,
    'translations': <String, dynamic>{'lang': 'en', 'name': name},
    'options': options,
  };

  Future<void> pumpSection(WidgetTester tester, ProductData product) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    Constant.session = SessionManager(prefs: prefs);
    // The section renders for the food module only.
    Constant.session.setModuleId(Constant.foodModuleId, isRefresh: false);

    await tester.pumpWidget(
      ChangeNotifierProvider<LanguageProvider>(
        create: (_) => LanguageProvider(),
        child: MaterialApp(
          // CustomCheckbox resolves its border through
          // `navigatorKey.currentContext!`, so the app under test has to own
          // that key or the checkbox throws before it paints.
          navigatorKey: navigatorKey,
          theme: buildKigenTheme(Brightness.light),
          home: Scaffold(
            body: BlocProvider<AddonSelectionCubit>(
              create: (_) => AddonSelectionCubit(groups: product.addonGroups),
              child: SingleChildScrollView(
                child: ProductAddonsSection(product: product),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('a paid group prices every card, free ones included', (
    WidgetTester tester,
  ) async {
    await pumpSection(
      tester,
      productWith(<Map<String, dynamic>>[
        groupOf('Formal Toppings', 'multiple', <Map<String, dynamic>>[
          option('Butter Cubes', 50),
          option('Yellow chesse', 0),
        ]),
      ]),
    );

    expect(find.text('Butter Cubes'), findsOneWidget);
    expect(find.text('Yellow chesse'), findsOneWidget);
    expect(find.text("50".currency), findsOneWidget);
    // The zero-price card keeps the column so the right edge stays straight.
    expect(find.text('addon_free'), findsOneWidget);
  });

  testWidgets('an all-free group draws no pricing column at all', (
    WidgetTester tester,
  ) async {
    await pumpSection(
      tester,
      productWith(<Map<String, dynamic>>[
        groupOf('Best for you', 'multiple', <Map<String, dynamic>>[
          option('Paneer Layer', 0),
          option('Butter Layer', 0),
        ]),
      ]),
    );

    expect(find.text('Paneer Layer'), findsOneWidget);
    expect(find.text('Butter Layer'), findsOneWidget);
    // Node 1956:7410: name and control, nothing else. "Free" would be a column.
    expect(find.text('addon_free'), findsNothing);
    expect(find.text("0".currency), findsNothing);
  });

  testWidgets('selection_type never changes the control — always a checkbox', (
    WidgetTester tester,
  ) async {
    await pumpSection(
      tester,
      productWith(<Map<String, dynamic>>[
        groupOf('Single', 'single', <Map<String, dynamic>>[
          option('Onion Layer', 0),
        ]),
        groupOf('Multi', 'multiple', <Map<String, dynamic>>[
          option('Paneer Layer', 0),
        ]),
      ]),
    );

    // Figma draws a radio for the single-select group; dropped by request in
    // favour of a checkbox everywhere, so neither card ever shows one — and
    // the earlier build's chip layout for free groups stays gone too.
    expect(find.text('Onion Layer'), findsOneWidget);
    expect(find.text('Paneer Layer'), findsOneWidget);
    expect(find.byType(CustomRadio<bool>), findsNothing);
    expect(find.byType(CustomCheckbox), findsNWidgets(2));
    expect(find.byType(VariantSelectorChip), findsNothing);
  });

  testWidgets(
    'a single-select group still replaces its pick, drawn as a checkbox',
    (WidgetTester tester) async {
      await pumpSection(
        tester,
        productWith(<Map<String, dynamic>>[
          groupOf('Single', 'single', <Map<String, dynamic>>[
            option('Onion Layer', 0),
            option('Garlic Layer', 0),
          ]),
        ]),
      );

      await tester.tap(find.text('Onion Layer'));
      await tester.pump();
      await tester.tap(find.text('Garlic Layer'));
      await tester.pump();

      final BuildContext context = tester.element(find.text('Onion Layer'));
      final AddonSelectionState state = context
          .read<AddonSelectionCubit>()
          .state;
      // Picking the second option must have dropped the first — a checkbox
      // that behaves like a radio, not one that accumulates like a real one.
      expect(state.selectedIds, [option('Garlic Layer', 0)['id']]);
    },
  );

  testWidgets('a single-select group never shows Clear, picked or not', (
    WidgetTester tester,
  ) async {
    await pumpSection(
      tester,
      productWith(<Map<String, dynamic>>[
        groupOf('Single', 'single', <Map<String, dynamic>>[
          option('Onion Layer', 0),
        ]),
      ]),
    );

    // The same checkbox that picks an option unpicks it, so there is nothing
    // left for a reset action to do.
    expect(find.text('clear'), findsNothing);

    await tester.tap(find.text('Onion Layer'));
    await tester.pump();

    expect(find.text('clear'), findsNothing);
  });

  testWidgets('a multi-select group shows Clear only at the fifth tick', (
    WidgetTester tester,
  ) async {
    const List<String> layers = [
      'Paneer Layer',
      'Butter Layer',
      'Onion Layer',
      'Cheese Layer',
      'Garlic Layer',
    ];

    await pumpSection(
      tester,
      productWith(<Map<String, dynamic>>[
        groupOf(
          'Multi',
          'multiple',
          layers.map((String name) => option(name, 0)).toList(),
          maxSelect: 6,
        ),
      ]),
    );

    expect(find.text('clear'), findsNothing);

    // Four is still quick to undo one at a time, so nothing is offered.
    for (final String name in layers.take(4)) {
      await tester.tap(find.text(name));
      await tester.pump();
      expect(find.text('clear'), findsNothing);
    }

    await tester.tap(find.text(layers.last));
    await tester.pump();
    // Five ticked: starting over by hand is now real work, so the reset appears.
    expect(find.text('clear'), findsOneWidget);
  });

  /// Node 2331:7796 — a full group greys what is left instead of taking the tap
  /// and complaining about it.
  group('a full group disables what is left', () {
    Color nameColour(WidgetTester tester, String text) {
      return tester
          .widget<Text>(
            find.descendant(
              of: find.ancestor(
                of: find.text(text),
                matching: find.byType(CustomTextLabel),
              ),
              matching: find.byType(Text),
            ),
          )
          .style!
          .color!;
    }

    testWidgets('an unpicked option greys out once the cap is hit', (
      WidgetTester tester,
    ) async {
      await pumpSection(
        tester,
        productWith(<Map<String, dynamic>>[
          groupOf(
            'Multi',
            'multiple',
            <Map<String, dynamic>>[
              option('Paneer Layer', 0),
              option('Butter Layer', 0),
            ],
            maxSelect: 1,
          ),
        ]),
      );

      final Color live = nameColour(tester, 'Butter Layer');

      await tester.tap(find.text('Paneer Layer'));
      await tester.pump();

      // One of one picked: the other card is now out of reach and says so.
      expect(nameColour(tester, 'Butter Layer'), isNot(live));

      // And the tap does nothing rather than raising a complaint.
      await tester.tap(find.text('Butter Layer'));
      await tester.pump();

      final AddonSelectionState state = tester
          .element(find.byType(ProductAddonsSection))
          .read<AddonSelectionCubit>()
          .state;
      expect(state.selectedIds, [option('Paneer Layer', 0)['id']]);
    });

    testWidgets('the picked option stays live so it can be undone', (
      WidgetTester tester,
    ) async {
      await pumpSection(
        tester,
        productWith(<Map<String, dynamic>>[
          groupOf(
            'Multi',
            'multiple',
            <Map<String, dynamic>>[
              option('Paneer Layer', 0),
              option('Butter Layer', 0),
            ],
            maxSelect: 1,
          ),
        ]),
      );

      await tester.tap(find.text('Paneer Layer'));
      await tester.pump();
      // Greying the shopper's own pick would trap them at the cap.
      await tester.tap(find.text('Paneer Layer'));
      await tester.pump();

      final AddonSelectionState state = tester
          .element(find.byType(ProductAddonsSection))
          .read<AddonSelectionCubit>()
          .state;
      expect(state.selectedIds, isEmpty);
    });

    testWidgets('a single-select group never disables its alternatives', (
      WidgetTester tester,
    ) async {
      await pumpSection(
        tester,
        productWith(<Map<String, dynamic>>[
          groupOf('Single', 'single', <Map<String, dynamic>>[
            option('Paneer Layer', 0),
            option('Butter Layer', 0),
          ]),
        ]),
      );

      await tester.tap(find.text('Paneer Layer'));
      await tester.pump();

      // At its cap of one, but tapping the other swaps rather than being
      // refused — so greying it would block a move that is allowed.
      await tester.tap(find.text('Butter Layer'));
      await tester.pump();

      final AddonSelectionState state = tester
          .element(find.byType(ProductAddonsSection))
          .read<AddonSelectionCubit>()
          .state;
      expect(state.selectedIds, [option('Butter Layer', 0)['id']]);
    });
  });

  testWidgets('a group that cannot reach five never offers Clear', (
    WidgetTester tester,
  ) async {
    // The threshold is a flat count, not the group's own ceiling — a group
    // capped below five simply never shows the action.
    await pumpSection(
      tester,
      productWith(<Map<String, dynamic>>[
        groupOf(
          'Small',
          'multiple',
          <Map<String, dynamic>>[
            option('Paneer Layer', 0),
            option('Butter Layer', 0),
          ],
          maxSelect: 2,
        ),
      ]),
    );

    await tester.tap(find.text('Paneer Layer'));
    await tester.pump();
    await tester.tap(find.text('Butter Layer'));
    await tester.pump();

    // Capped out at two, and still no Clear.
    expect(find.text('clear'), findsNothing);
  });
}

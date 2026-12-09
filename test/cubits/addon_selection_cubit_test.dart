import 'package:flutter_test/flutter_test.dart';
import 'package:project/cubits/addonSelectionCubit.dart';
import 'package:project/models/addon.dart';

/// The price in the product detail action bar comes from this cubit and so do
/// the ids sent to the cart, so both the ceiling rule and the arithmetic are
/// worth pinning. Nothing here can block Add to Cart: no add-on group is
/// mandatory.
void main() {
  AddonGroup buildGroup({
    required String id,
    String selectionType = 'multiple',
    int maxSelect = 0,
    List<double> prices = const [10, 20, 30],
  }) {
    return AddonGroup.fromJson({
      'id': id,
      'name': 'Group $id',
      'selection_type': selectionType,
      'max_select': maxSelect,
      'options': [
        for (int i = 0; i < prices.length; i++)
          {'id': '$id-$i', 'name': 'Option $i', 'price': prices[i]},
      ],
    });
  }

  group('single-select', () {
    test('replaces the pick instead of adding to it', () {
      final AddonGroup g = buildGroup(id: 'a', selectionType: 'single');
      final AddonSelectionCubit cubit = AddonSelectionCubit(groups: [g]);

      cubit.toggle('a', 'a-0');
      cubit.toggle('a', 'a-1');

      expect(cubit.state.pickedIn('a'), {'a-1'});
    });

    test('clears when the current pick is re-tapped', () {
      final AddonGroup g = buildGroup(id: 'a', selectionType: 'single');
      final AddonSelectionCubit cubit = AddonSelectionCubit(groups: [g]);

      cubit.toggle('a', 'a-0');
      cubit.toggle('a', 'a-0');

      expect(cubit.state.pickedIn('a'), isEmpty);
    });
  });

  group('multi-select', () {
    test('accumulates picks', () {
      final AddonSelectionCubit cubit = AddonSelectionCubit(
        groups: [buildGroup(id: 'a')],
      );

      cubit.toggle('a', 'a-0');
      cubit.toggle('a', 'a-1');

      expect(cubit.state.pickedIn('a'), {'a-0', 'a-1'});
    });

    test('un-picks on a second tap', () {
      final AddonSelectionCubit cubit = AddonSelectionCubit(
        groups: [buildGroup(id: 'a')],
      );

      cubit.toggle('a', 'a-0');
      cubit.toggle('a', 'a-0');

      expect(cubit.state.pickedIn('a'), isEmpty);
    });

    test('refuses a pick past max_select and reports the refusal', () {
      final AddonSelectionCubit cubit = AddonSelectionCubit(
        groups: [buildGroup(id: 'a', maxSelect: 2)],
      );

      expect(cubit.toggle('a', 'a-0'), isTrue);
      expect(cubit.toggle('a', 'a-1'), isTrue);
      // The caller shows a message on false — silently dropping the tap would
      // read as a dead control.
      expect(cubit.toggle('a', 'a-2'), isFalse);
      expect(cubit.state.pickedIn('a'), {'a-0', 'a-1'});
    });
  });

  group('no group is ever mandatory', () {
    test('a required flag on the wire is ignored, not enforced', () {
      // The panel still sends `is_required`/`min_select` and will drop them
      // later. Until then a flagged group must behave exactly like any other,
      // or an order the shopper is entitled to place gets blocked.
      final AddonGroup flagged = AddonGroup.fromJson({
        'id': 'a',
        'name': 'Group a',
        'selection_type': 'single',
        'is_required': true,
        'min_select': 2,
        'options': [
          {'id': 'a-0', 'name': 'Option 0', 'price': 10},
        ],
      });

      expect(flagged.effectiveMax, 1);
      expect(flagged.options, hasLength(1));
    });

    test('picking nothing at all sends an empty payload, not a refusal', () {
      final AddonSelectionCubit cubit = AddonSelectionCubit(
        groups: [
          buildGroup(id: 'a'),
          buildGroup(id: 'b'),
        ],
      );

      expect(cubit.state.selectedIds, isEmpty);
      expect(cubit.state.isEmpty, isTrue);
      expect(cubit.addonTotal, 0);
    });
  });

  group('clear', () {
    test('empties one group and leaves the others alone', () {
      final AddonSelectionCubit cubit = AddonSelectionCubit(
        groups: [
          buildGroup(id: 'a'),
          buildGroup(id: 'b'),
        ],
      );

      cubit.toggle('a', 'a-0');
      cubit.toggle('b', 'b-0');
      cubit.clearGroup('a');

      expect(cubit.state.pickedIn('a'), isEmpty);
      expect(cubit.state.pickedIn('b'), {'b-0'});
    });
  });

  group('pricing and payload', () {
    test('addonTotal sums the picked options across groups', () {
      final AddonSelectionCubit cubit = AddonSelectionCubit(
        groups: [
          buildGroup(id: 'a', prices: const [10, 20, 30]),
          buildGroup(id: 'b', prices: const [5, 15]),
        ],
      );

      cubit.toggle('a', 'a-0'); // 10
      cubit.toggle('a', 'a-2'); // 30
      cubit.toggle('b', 'b-1'); // 15

      expect(cubit.addonTotal, 55);
    });

    test('free options cost nothing', () {
      final AddonSelectionCubit cubit = AddonSelectionCubit(
        groups: [
          buildGroup(id: 'a', prices: const [0, 0]),
        ],
      );

      cubit.toggle('a', 'a-0');

      expect(cubit.addonTotal, 0);
    });

    test('selectedIds flattens every group for selected_addon_ids[]', () {
      final AddonSelectionCubit cubit = AddonSelectionCubit(
        groups: [
          buildGroup(id: 'a'),
          buildGroup(id: 'b'),
        ],
      );

      cubit.toggle('a', 'a-0');
      cubit.toggle('b', 'b-1');

      expect(cubit.state.selectedIds, containsAll(<String>['a-0', 'b-1']));
      expect(cubit.state.selectedIds, hasLength(2));
    });

    test('nothing picked sends nothing', () {
      final AddonSelectionCubit cubit = AddonSelectionCubit(
        groups: [buildGroup(id: 'a')],
      );

      expect(cubit.state.selectedIds, isEmpty);
      expect(cubit.state.isEmpty, isTrue);
    });

    test('a toggle for an unknown group is ignored, not crashed on', () {
      final AddonSelectionCubit cubit = AddonSelectionCubit(
        groups: [buildGroup(id: 'a')],
      );

      expect(cubit.toggle('nope', 'x'), isFalse);
      expect(cubit.state.selectedIds, isEmpty);
    });
  });
}

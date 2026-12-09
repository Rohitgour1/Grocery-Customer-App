import 'package:flutter_test/flutter_test.dart';
import 'package:project/cubits/productAddonGroupsCubit.dart';
import 'package:project/models/addon.dart';

/// The sheet keys its [AddonSelectionCubit] provider on
/// [ProductAddonGroupsState.signature], because that cubit takes its groups at
/// construction: get the signature wrong and the provider keeps the empty-rule
/// cubit it was built with while the fetch was still in flight, and every tick
/// in the sheet is silently refused. Same failure the product page hit when its
/// placeholder and its real fetch shared one key.
///
/// The fetch itself is not covered: `sendApiRequest` holds its own `http`
/// client with no seam to stub, which is what the API-failure plan's Phase 4
/// exists to fix.
void main() {
  Map<String, dynamic> groupOf(String id, String name) => <String, dynamic>{
    'id': id,
    'selection_type': 'multiple',
    'max_select': 5,
    'status': 1,
    'translations': <String, dynamic>{'lang': 'en', 'name': name},
    'options': <Map<String, dynamic>>[
      <String, dynamic>{
        'id': '$id-o',
        'price': 10,
        'status': 1,
        'translations': <String, dynamic>{'lang': 'en', 'name': 'Cheese'},
      },
    ],
  };

  List<AddonGroup> parsed(List<Map<String, dynamic>> raw) =>
      parseAddonGroupList(raw);

  test('starts empty, so a sheet can open before the fetch lands', () {
    const ProductAddonGroupsState state = ProductAddonGroupsState();

    expect(state.status, ProductAddonGroupsStatus.initial);
    expect(state.groups, isEmpty);
    expect(state.hasGroups, isFalse);
    expect(state.signature, isEmpty);
  });

  test('the signature changes when the groups arrive', () {
    const ProductAddonGroupsState before = ProductAddonGroupsState();
    final ProductAddonGroupsState after = ProductAddonGroupsState(
      status: ProductAddonGroupsStatus.loaded,
      groups: parsed(<Map<String, dynamic>>[
        groupOf('6', 'Formal Toppings'),
        groupOf('9', 'Best for you'),
      ]),
    );

    expect(after.hasGroups, isTrue);
    expect(after.signature, isNot(before.signature));
    expect(after.signature, "6,9");
  });

  test('a loaded-but-empty product keeps the sheet a plain variant list', () {
    const ProductAddonGroupsState state = ProductAddonGroupsState(
      status: ProductAddonGroupsStatus.loaded,
    );

    expect(state.hasGroups, isFalse);
    // Same signature as initial: nothing arrived, so nothing needs rebuilding.
    expect(state.signature, const ProductAddonGroupsState().signature);
  });

  test('a failed fetch is indistinguishable from no add-ons, by design', () {
    const ProductAddonGroupsState state = ProductAddonGroupsState(
      status: ProductAddonGroupsStatus.failed,
    );

    expect(state.hasGroups, isFalse);
    expect(state.groups, isEmpty);
  });

  test('the cubit can be closed while its request is still in flight', () {
    final ProductAddonGroupsCubit cubit = ProductAddonGroupsCubit();
    cubit.close();

    // The sheet is dismissable mid-fetch; emitting after close would throw.
    expect(() => cubit.load(productId: "1"), returnsNormally);
  });
}

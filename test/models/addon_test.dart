import 'package:flutter_test/flutter_test.dart';
import 'package:project/models/addon.dart';

/// The customise sheet applies these rules, so they are the part worth
/// pinning. Only a ceiling exists: add-ons are never mandatory, so nothing here
/// can block an order — a wrong `effectiveMax` merely lets an over-pick reach
/// the server to be rejected.
void main() {
  group('AddonOption', () {
    test('reads the resolved customer shape', () {
      final AddonOption option = AddonOption.fromJson({
        'id': 3,
        'name': 'Extra Cheese',
        'price': 25,
      });

      expect(option.id, '3');
      expect(option.name, 'Extra Cheese');
      expect(option.price, 25);
      expect(option.isFree, isFalse);
    });

    test('a zero price is Free, not missing', () {
      final AddonOption option = AddonOption.fromJson({
        'id': 8,
        'name': 'Yellow chesse',
        'price': 0,
      });

      expect(option.isFree, isTrue);
    });

    test('survives nulls rather than throwing', () {
      final AddonOption option = AddonOption.fromJson({
        'id': null,
        'name': null,
        'price': null,
      });

      expect(option.id, '');
      expect(option.name, '');
      expect(option.price, 0);
    });
  });

  group('AddonGroup selection rules', () {
    AddonGroup build({
      String selectionType = 'multiple',
      int maxSelect = 0,
      int optionCount = 4,
    }) {
      return AddonGroup.fromJson({
        'id': 6,
        'name': 'Toppings',
        'selection_type': selectionType,
        'max_select': maxSelect,
        'options': List.generate(
          optionCount,
          (int i) => {'id': i, 'name': 'Option $i', 'price': i},
        ),
      });
    }

    test('single-select accepts exactly one whatever max_select says', () {
      expect(build(selectionType: 'single', maxSelect: 5).effectiveMax, 1);
    });

    test('multi-select with no ceiling allows every option', () {
      expect(build(maxSelect: 0, optionCount: 4).effectiveMax, 4);
    });

    test('multi-select honours its ceiling', () {
      expect(build(maxSelect: 2).effectiveMax, 2);
    });

    test('an unknown selection_type is treated as multiple', () {
      // The permissive reading: rendering a single-select as multi lets the
      // server reject an over-pick, while the reverse would silently block a
      // valid order.
      expect(build(selectionType: 'radio').isSingleSelect, isFalse);
    });

    test('a missing selection_type defaults to multiple', () {
      final AddonGroup group = AddonGroup.fromJson({
        'id': 1,
        'name': 'Sides',
        'options': const [],
      });

      expect(group.selectionType, 'multiple');
      expect(group.isSingleSelect, isFalse);
    });

    test('is_required and min_select are read by nothing', () {
      // Add-ons are never mandatory. The panel still sends both fields and will
      // drop them later; parsing must not start depending on either, or that
      // removal turns into a behaviour change.
      final Map<String, dynamic> flagged = <String, dynamic>{
        'id': 6,
        'name': 'Toppings',
        'selection_type': 'multiple',
        'is_required': true,
        'min_select': 3,
        'max_select': 2,
        'options': const [],
      };

      expect(
        AddonGroup.fromJson(flagged).toJson().containsKey('is_required'),
        isFalse,
      );
      expect(
        AddonGroup.fromJson(flagged).toJson().containsKey('min_select'),
        isFalse,
      );
      expect(AddonGroup.fromJson(flagged).effectiveMax, 2);
    });
  });

  group('parsing lists', () {
    test('an absent addon_groups means no customise step', () {
      expect(parseAddonGroupList(null), isEmpty);
      expect(parseAddonGroupList('nonsense'), isEmpty);
      expect(parseAddonGroupList(const []), isEmpty);
    });

    test('parses the product-detail payload', () {
      final List<AddonGroup> groups = parseAddonGroupList([
        {
          'id': 6,
          'name': 'Jalepino Dip',
          'selection_type': 'single',
          'is_required': true,
          'min_select': 0,
          'max_select': 1,
          'options': [
            {'id': 8, 'name': 'Yellow chesse', 'price': 0},
            {'id': 10, 'name': 'withmilk', 'price': 120},
          ],
        },
      ]);

      expect(groups, hasLength(1));
      expect(groups.first.isSingleSelect, isTrue);
      // `is_required: true` on the wire changes nothing.
      expect(groups.first.effectiveMax, 1);
      expect(groups.first.options.map((AddonOption o) => o.name), [
        'Yellow chesse',
        'withmilk',
      ]);
    });

    test('selected add-ons on a cart or order line read the same shape', () {
      final List<AddonOption> picked = parseSelectedAddons([
        {'id': 3, 'name': 'Extra Cheese', 'price': 25},
        {'id': 5, 'name': 'Jalapeno', 'price': 15},
      ]);

      expect(picked.map((AddonOption a) => a.price).toList(), [25, 15]);
    });

    test('no selected add-ons is an empty list, never null', () {
      expect(parseSelectedAddons(null), isEmpty);
    });
  });

  /// Captured from `POST customer/product_by_id` (id 315, module 4) on
  /// egrocer.thewrteam.in. Every request carries `Content-Language`, so the
  /// backend nulls the flat `name` and answers the chosen language under
  /// `translations`. Reading the flat key alone left every chip blank.
  group('live product_by_id shape', () {
    List<Map<String, dynamic>> livePayload() => [
      {
        'id': 6,
        'name': null,
        'selection_type': 'multiple',
        'is_required': true,
        'min_select': 1,
        'max_select': 5,
        'status': 1,
        'row_order': 1,
        'translations': {'lang': 'en', 'name': 'Jalepino Dip'},
        'options': [
          {
            'id': 10,
            'name': null,
            'price': 120,
            'status': 1,
            'row_order': 1,
            'translations': {'lang': 'en', 'name': 'withmilk'},
          },
          {
            'id': 8,
            'name': null,
            'price': 0,
            'status': 1,
            'row_order': 0,
            'translations': {'lang': 'en', 'name': 'Yellow chesse'},
          },
        ],
      },
      {
        'id': 9,
        'name': null,
        'selection_type': 'single',
        'is_required': false,
        'min_select': 0,
        'max_select': 1,
        'status': 1,
        'row_order': 0,
        'translations': {'lang': 'en', 'name': 'Not'},
        'options': [
          {
            'id': 12,
            'name': null,
            'price': 0,
            'status': 1,
            'row_order': 0,
            'translations': {'lang': 'en', 'name': 'mayo'},
          },
        ],
      },
    ];

    test('names come from translations when the flat key is null', () {
      final List<AddonGroup> groups = parseAddonGroupList(livePayload());

      expect(groups.map((AddonGroup g) => g.name), ['Not', 'Jalepino Dip']);
      expect(groups.last.options.map((AddonOption o) => o.name), [
        'Yellow chesse',
        'withmilk',
      ]);
    });

    test('groups and options follow row_order, not payload order', () {
      final List<AddonGroup> groups = parseAddonGroupList(livePayload());

      expect(groups.map((AddonGroup g) => g.id), ['9', '6']);
      expect(groups.last.options.map((AddonOption o) => o.id), ['8', '10']);
    });

    test('a group the seller switched off is not offered', () {
      final List<Map<String, dynamic>> payload = livePayload();
      payload.first['status'] = 0;

      final List<AddonGroup> groups = parseAddonGroupList(payload);

      expect(groups.map((AddonGroup g) => g.id), ['9']);
    });

    test('an option the seller switched off is not offered', () {
      final List<Map<String, dynamic>> payload = livePayload();
      (payload.first['options'] as List).first['status'] = 0;

      final List<AddonGroup> groups = parseAddonGroupList(payload);

      expect(groups.last.options.map((AddonOption o) => o.name), [
        'Yellow chesse',
      ]);
    });

    test('a group flagged required on the wire demands nothing', () {
      // Group 7 live: `is_required: true` alongside `min_select: 0`. Both are
      // ignored — the shopper may leave it untouched.
      final List<AddonGroup> groups = parseAddonGroupList([
        {
          'id': 7,
          'name': null,
          'selection_type': 'single',
          'is_required': true,
          'min_select': 0,
          'max_select': 1,
          'status': 1,
          'row_order': 0,
          'translations': {'lang': 'en', 'name': 'Reacer'},
          'options': [
            {
              'id': 9,
              'price': 0,
              'status': 1,
              'translations': {'lang': 'en', 'name': 'sauce'},
            },
          ],
        },
      ]);

      expect(groups.single.name, 'Reacer');
      expect(groups.single.effectiveMax, 1);
    });

    test('the cart echo carries no status and stays visible', () {
      // `selected_addons` is the pick read back, not an offer — filtering it on
      // a missing `status` would erase what the shopper already chose.
      final List<AddonOption> picked = parseSelectedAddons([
        {'id': 10, 'name': 'withmilk', 'price': 120},
      ]);

      expect(picked.single.name, 'withmilk');
    });

    test('a round trip through toJson survives the flat-name fallback', () {
      final AddonGroup group = parseAddonGroupList(livePayload()).last;
      final AddonGroup restored = AddonGroup.fromJson(group.toJson());

      expect(restored.name, 'Jalepino Dip');
      expect(restored.options.map((AddonOption o) => o.name), [
        'Yellow chesse',
        'withmilk',
      ]);
    });
  });

  /// Fields the backend added after the first pass, captured from product 315
  /// on `egrocer.thewrteam.in`: the group now declares its own `type`, carries
  /// a `sub_title` beside its name, and every option carries
  /// `discounted_price`.
  group('group type, sub_title and discounted_price', () {
    Map<String, dynamic> optionOf(
      int id,
      String name,
      num price, {
      Object? discounted,
    }) => <String, dynamic>{
      'id': id,
      'name': null,
      'price': price,
      'discounted_price': discounted,
      'status': 1,
      'row_order': 0,
      'translations': {'lang': 'en', 'name': name},
    };

    Map<String, dynamic> groupOf(
      int id,
      String name,
      String type,
      List<Map<String, dynamic>> options, {
      Object? subTitle,
    }) => <String, dynamic>{
      'id': id,
      'name': null,
      'type': type,
      'selection_type': 'multiple',
      'is_required': true,
      'max_select': 3,
      'status': 1,
      'row_order': 0,
      'translations': {'lang': 'en', 'name': name, 'sub_title': subTitle},
      'options': options,
    };

    test('a declared free group draws no pricing column', () {
      final AddonGroup group = parseAddonGroupList([
        groupOf(6, 'Jalepino Dip', 'free', [
          optionOf(8, 'Yellow chesse', 0),
          optionOf(10, 'withmilk', 0),
        ]),
      ]).single;

      expect(group.type, 'free');
      expect(group.isPaid, isFalse);
    });

    test('a declared paid group is paid', () {
      final AddonGroup group = parseAddonGroupList([
        groupOf(10, 'dip', 'paid', [
          optionOf(14, 'white', 70),
          optionOf(15, 'yellow', 0.01),
        ]),
      ]).single;

      expect(group.isPaid, isTrue);
    });

    test('a priced option makes a mistyped "free" group paid anyway', () {
      // Otherwise the shopper is charged for something whose price the card
      // never showed.
      final AddonGroup group = parseAddonGroupList([
        groupOf(6, 'Jalepino Dip', 'free', [optionOf(8, 'Cheese', 70)]),
      ]).single;

      expect(group.isPaid, isTrue);
    });

    test('a paid group whose options are all zero still reads Free', () {
      final AddonGroup group = parseAddonGroupList([
        groupOf(10, 'dip', 'paid', [optionOf(14, 'white', 0)]),
      ]).single;

      // The column stays — the seller called it paid — and the amount in it is
      // the option's own zero.
      expect(group.isPaid, isTrue);
      expect(group.options.single.isFree, isTrue);
    });

    test('a null discounted_price is not a discount to zero', () {
      final AddonOption option = parseAddonGroupList([
        groupOf(10, 'dip', 'paid', [optionOf(14, 'white', 70)]),
      ]).single.options.single;

      expect(option.discountedPrice, isNull);
      expect(option.hasDiscount, isFalse);
      expect(option.effectivePrice, 70);
      expect(option.isFree, isFalse);
    });

    test('a real discount prices the option at the lower amount', () {
      final AddonOption option = parseAddonGroupList([
        groupOf(10, 'dip', 'paid', [
          optionOf(14, 'white', 70, discounted: 50),
        ]),
      ]).single.options.single;

      expect(option.hasDiscount, isTrue);
      expect(option.effectivePrice, 50);
      expect(option.price, 70);
    });

    test('a discount equal to or above the price is not one', () {
      final List<AddonOption> options = parseAddonGroupList([
        groupOf(10, 'dip', 'paid', [
          optionOf(14, 'same', 70, discounted: 70),
          optionOf(15, 'higher', 70, discounted: 90),
        ]),
      ]).single.options;

      expect(options.every((AddonOption o) => !o.hasDiscount), isTrue);
      expect(options.map((AddonOption o) => o.effectivePrice), [70, 70]);
    });

    test('sub_title is read when the seller wrote one, empty when null', () {
      final List<AddonGroup> groups = parseAddonGroupList([
        groupOf(6, 'Jalepino Dip', 'free', [optionOf(8, 'Cheese', 0)]),
        groupOf(
          10,
          'dip',
          'paid',
          [optionOf(14, 'white', 70)],
          subTitle: 'Add your Favorite Ingredients',
        ),
      ]);

      expect(groups.first.subTitle, isEmpty);
      expect(groups.last.subTitle, 'Add your Favorite Ingredients');
    });

    test('the new fields survive a toJson round trip', () {
      final AddonGroup group = parseAddonGroupList([
        groupOf(
          10,
          'dip',
          'paid',
          [optionOf(14, 'white', 70, discounted: 50)],
          subTitle: 'Add your Favorite Ingredients',
        ),
      ]).single;
      final AddonGroup restored = AddonGroup.fromJson(group.toJson());

      expect(restored.type, 'paid');
      expect(restored.isPaid, isTrue);
      expect(restored.subTitle, 'Add your Favorite Ingredients');
      expect(restored.options.single.discountedPrice, 50);
      expect(restored.options.single.effectivePrice, 50);
    });

    test('max_select 0 means unlimited, matching the seller contract', () {
      final AddonGroup group = parseAddonGroupList([
        <String, dynamic>{
          'id': 11,
          'type': 'free',
          'selection_type': 'multiple',
          'max_select': 0,
          'status': 1,
          'translations': {'lang': 'en', 'name': 'Anything'},
          'options': [
            optionOf(1, 'a', 0),
            optionOf(2, 'b', 0),
            optionOf(3, 'c', 0),
          ],
        },
      ]).single;

      expect(group.effectiveMax, 3);
    });
  });
}

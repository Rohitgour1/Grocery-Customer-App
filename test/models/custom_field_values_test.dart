import 'package:flutter_test/flutter_test.dart';
import 'package:project/models/customField.dart';

/// `customer/user_details` moved from a flat `custom_field_values` map to a
/// `custom_fields` list carrying each definition's own `value` (2026-08-18),
/// while `api/sellers/edit/{id}` still answers with the map. Both shapes have
/// to parse, or a form silently prefills blank over answers the user saved.
void main() {
  group('CustomFieldValues.fromRecord', () {
    test('reads the flat map that the seller endpoint still sends', () {
      final CustomFieldValues values = CustomFieldValues.fromRecord({
        'custom_field_values': {
          '13': 'test111',
          '16': 'sellers/1772779925_48948.jpg',
        },
      });

      expect(values['13'], 'test111');
      expect(values['16'], 'sellers/1772779925_48948.jpg');
    });

    test('reads the definition list that user_details now sends', () {
      final CustomFieldValues values = CustomFieldValues.fromRecord({
        'custom_fields': [
          {
            'id': 9,
            'type': 'text',
            'is_required': false,
            'value': 'answered',
            'translations': {'lang': 'en', 'name': 'test', 'options': null},
          },
        ],
      });

      // Ids arrive as ints in this shape and as string keys in the other one.
      expect(values['9'], 'answered');
    });

    test('a definition the user left blank is not a stored value', () {
      final CustomFieldValues values = CustomFieldValues.fromRecord({
        'custom_fields': [
          {'id': 9, 'type': 'text', 'value': null},
        ],
      });

      // isNotEmpty is what decides whether an edit form re-seeds, so an
      // unanswered field must not make the record look filled in.
      expect(values.isEmpty, isTrue);
    });

    test('the flat map wins when a body somehow carries both', () {
      final CustomFieldValues values = CustomFieldValues.fromRecord({
        'custom_field_values': {'9': 'from map'},
        'custom_fields': [
          {'id': 9, 'value': 'from list'},
        ],
      });

      expect(values['9'], 'from map');
    });

    test('a body with neither key is empty, not a throw', () {
      expect(CustomFieldValues.fromRecord({'id': 422}).isEmpty, isTrue);
    });

    test('checkbox values stay lists through either shape', () {
      expect(
        CustomFieldValues.fromRecord({
          'custom_fields': [
            {
              'id': 4,
              'value': ['a', 'b'],
            },
          ],
        })['4'],
        <String>['a', 'b'],
      );
    });
  });
}

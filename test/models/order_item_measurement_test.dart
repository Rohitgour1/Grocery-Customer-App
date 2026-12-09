import 'package:flutter_test/flutter_test.dart';
import 'package:project/models/order.dart';

/// Guards the "10 null" regression: `unit` is null on most order rows, and
/// `json['unit'].toString()` turned that into the literal string "null", which
/// every `?? ""` downstream happily passed through to the screen.
void main() {
  Map<String, dynamic> item({
    Object? measurement,
    Object? unit,
    Object? attributeValues,
  }) => <String, dynamic>{
    'measurement': measurement,
    'unit': unit,
    if (attributeValues != null) 'attribute_values': attributeValues,
  };

  List<Map<String, dynamic>> attrs(String value, String name) => [
    {
      'id': 1,
      'attribute_id': 4,
      'value': value,
      'sequence': 0,
      'attribute': {
        'id': 4,
        'translations': {'lang': 'en', 'name': name},
      },
    },
  ];

  group('OrderItem.measurementLabel', () {
    test('a real unit is appended', () {
      final o = OrderItem.fromJson(item(measurement: 10, unit: 'pack'));
      expect(o.measurementLabel, '10 pack');
    });

    test('a null unit falls back to the attribute name', () {
      final o = OrderItem.fromJson(
        item(measurement: 200, unit: null, attributeValues: attrs('200', 'ML')),
      );
      expect(o.measurementLabel, '200 ML');
    });

    test('no unit and no attributes leaves the bare measurement', () {
      final o = OrderItem.fromJson(item(measurement: 12, unit: null));
      expect(o.measurementLabel, '12');
    });

    test('never renders the string "null"', () {
      for (final o in [
        OrderItem.fromJson(item(measurement: 10, unit: null)),
        OrderItem.fromJson(item(measurement: 10, unit: 'null')),
        OrderItem.fromJson(item(measurement: 10)),
      ]) {
        expect(o.measurementLabel.contains('null'), isFalse);
      }
    });

    test('a missing measurement yields an empty label, not "null"', () {
      final o = OrderItem.fromJson(item(unit: 'pack'));
      expect(o.measurementLabel, '');
    });
  });
}

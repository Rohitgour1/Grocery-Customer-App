import 'package:flutter_test/flutter_test.dart';
import 'package:project/models/settings.dart';

void main() {
  group('SettingsData.fromJson favorite_product_ids', () {
    test('reads a list of ids', () {
      final data = SettingsData.fromJson({
        'favorite_product_ids': [12, '34'],
      });
      expect(data.favoriteProductIds, ['12', '34']);
    });

    test('tolerates the shapes Laravel sends for an empty value', () {
      for (final Object? value in [null, '', {}, 0]) {
        final data = SettingsData.fromJson({'favorite_product_ids': value});
        expect(data.favoriteProductIds, isEmpty, reason: '$value');
      }
    });
  });
}

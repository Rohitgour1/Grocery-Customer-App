import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

/// A product sits in one prescription group at most, so the cart never stacks
/// a single and a shared prescription for the same medicine.
void main() {
  group('PrescriptionProvider one group per product', () {
    test('groupIndexOf finds single and shared groups', () {
      final PrescriptionProvider rx = PrescriptionProvider();
      rx.createGroupForSingle('505', [File('a.jpg')]);
      rx.selectAll(['508', '506']);
      rx.createGroupFromSelection([File('b.jpg')]);

      expect(rx.groupIndexOf('505'), 0);
      expect(rx.groupIndexOf('506'), 1);
      expect(rx.groupIndexOf('508'), 1);
      expect(rx.groupIndexOf('999'), -1);
      expect(rx.coveringGroupNumber('508'), 2);
    });

    test('a grouped product gets no second single group', () {
      final PrescriptionProvider rx = PrescriptionProvider();
      rx.selectAll(['505', '506']);
      rx.createGroupFromSelection([File('a.jpg')]);

      rx.createGroupForSingle('505', [File('b.jpg')]);

      expect(rx.groups, hasLength(1));
      expect(rx.groups.single.images, hasLength(1));
    });

    test('a grouped product cannot be selected for a shared group', () {
      final PrescriptionProvider rx = PrescriptionProvider();
      rx.createGroupForSingle('505', [File('a.jpg')]);

      rx.toggleSelect('505');
      rx.selectAll(['505', '506']);

      expect(rx.selectedVariantIds, ['506']);
    });

    test('deleting its group frees the product again', () {
      final PrescriptionProvider rx = PrescriptionProvider();
      rx.createGroupForSingle('505', [File('a.jpg')]);

      rx.removeGroup(0);
      rx.toggleSelect('505');

      expect(rx.selectedVariantIds, ['505']);
    });
  });
}
